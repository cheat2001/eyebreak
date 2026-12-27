package com.eyebreak.app.ui.screens

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.eyebreak.app.models.*
import com.eyebreak.app.services.TimerViewModel
import com.eyebreak.app.ui.components.*

@Composable
fun BreakSettingsScreen(viewModel: TimerViewModel) {
    val settings by viewModel.settings.collectAsState()
    val theme = ColorTheme.defaultTheme

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(bottom = 24.dp)
    ) {
        // Timing
        item { SectionHeader("Timing") }
        item {
            SettingsCard {
                SliderCard(
                    title = "Work Interval",
                    value = settings.workIntervalMinutes,
                    unit = "min",
                    valueRange = 10f..60f,
                    onValueChange = { viewModel.updateSettings { s -> s.copy(workIntervalMinutes = it) } }
                )
                Divider(modifier = Modifier.padding(vertical = 4.dp))
                SliderCard(
                    title = "Break Duration",
                    value = settings.breakDurationSeconds,
                    unit = "sec",
                    valueRange = 10f..120f,
                    onValueChange = { viewModel.updateSettings { s -> s.copy(breakDurationSeconds = it) } }
                )
                Divider(modifier = Modifier.padding(vertical = 4.dp))
                SliderCard(
                    title = "Pre-Break Warning",
                    value = settings.preBreakWarningSeconds,
                    unit = "sec",
                    valueRange = 10f..60f,
                    onValueChange = { viewModel.updateSettings { s -> s.copy(preBreakWarningSeconds = it) } }
                )
            }
        }

        // Break Style
        item { SectionHeader("Break Style") }
        item {
            SettingsCard {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 6.dp),
                    horizontalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    BreakStyle.entries.forEach { style ->
                        BreakStyleCard(
                            style = style,
                            isSelected = settings.breakStyle == style,
                            theme = theme,
                            onClick = { viewModel.updateSettings { s -> s.copy(breakStyle = style) } },
                            modifier = Modifier.weight(1f)
                        )
                    }
                }

                Spacer(Modifier.height(8.dp))
                Text(
                    text = settings.breakStyle.description,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }

        // During a Break
        item { SectionHeader("During a Break") }
        item {
            SettingsCard {
                SettingsToggleRow(
                    title = "Allow Skipping Breaks",
                    subtitle = if (settings.allowSkippingBreaks)
                        "Breaks can be skipped or postponed"
                    else
                        "Breaks run to the end",
                    checked = settings.allowSkippingBreaks,
                    onCheckedChange = { viewModel.updateSettings { s -> s.copy(allowSkippingBreaks = it) } }
                )
            }
        }

        // Eye Exercise
        item { SectionHeader("Eye Exercise") }
        item {
            SettingsCard {
                SliderCard(
                    title = "Exercise Interval",
                    value = settings.exerciseIntervalSeconds,
                    unit = "sec",
                    valueRange = 2f..10f,
                    onValueChange = { viewModel.updateSettings { s -> s.copy(exerciseIntervalSeconds = it) } }
                )
                Divider(modifier = Modifier.padding(vertical = 4.dp))
                SliderCard(
                    title = "Exercise Duration",
                    value = settings.eyeExerciseDurationSeconds / 60,
                    unit = "min",
                    valueRange = 1f..30f,
                    onValueChange = { viewModel.updateSettings { s -> s.copy(eyeExerciseDurationSeconds = it * 60) } }
                )
                Spacer(Modifier.height(4.dp))
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Icon(
                        Icons.Default.Info,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.size(16.dp)
                    )
                    Text(
                        "Exercise interval controls how long to hold each eye position",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }

        // Goals
        item { SectionHeader("Goals") }
        item {
            SettingsCard {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Column {
                        Text("Daily Break Goal", style = MaterialTheme.typography.bodyLarge)
                        Text(
                            "Set a target for breaks each day",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        FilledTonalIconButton(
                            onClick = {
                                if (settings.dailyBreakGoal > 1)
                                    viewModel.updateSettings { s -> s.copy(dailyBreakGoal = s.dailyBreakGoal - 1) }
                            },
                            modifier = Modifier.size(36.dp)
                        ) {
                            Icon(Icons.Default.Remove, contentDescription = "Decrease")
                        }
                        Text(
                            "${settings.dailyBreakGoal}",
                            style = MaterialTheme.typography.titleLarge
                        )
                        FilledTonalIconButton(
                            onClick = {
                                if (settings.dailyBreakGoal < 100)
                                    viewModel.updateSettings { s -> s.copy(dailyBreakGoal = s.dailyBreakGoal + 1) }
                            },
                            modifier = Modifier.size(36.dp)
                        ) {
                            Icon(Icons.Default.Add, contentDescription = "Increase")
                        }
                    }
                }
            }
        }
    }
}
