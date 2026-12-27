package com.eyebreak.app.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Shuffle
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.eyebreak.app.models.*
import com.eyebreak.app.services.TimerViewModel
import com.eyebreak.app.ui.components.*

@Composable
fun AppearanceScreen(viewModel: TimerViewModel) {
    val settings by viewModel.settings.collectAsState()

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(bottom = 24.dp)
    ) {
        // Theme
        item { SectionHeader("Theme") }
        item {
            SettingsCard {
                Text(
                    "Applies to the break screen and to ambient and water reminders.",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Spacer(Modifier.height(12.dp))
                ThemeGallery(
                    selectedId = settings.themeChoice,
                    onSelect = { choice ->
                        viewModel.updateSettings { s -> s.copy(themeChoice = choice) }
                    }
                )
            }
        }

        // Preview
        item { SectionHeader("Preview") }
        item {
            val theme = when (settings.themeChoice) {
                "standard" -> ColorTheme.defaultTheme
                "random" -> ColorTheme.randomTheme()
                else -> BuiltInTheme.named(settings.themeChoice)?.theme ?: ColorTheme.defaultTheme
            }
            SettingsCard {
                ThemePreviewCard(theme = theme)
            }
        }

        // Per-surface
        item { SectionHeader("Break Screen") }
        item {
            SettingsCard {
                ThemeGallery(
                    selectedId = settings.breakOverlayThemeId.ifEmpty { settings.themeChoice },
                    onSelect = { choice ->
                        viewModel.updateSettings { s -> s.copy(breakOverlayThemeId = choice) }
                    }
                )
            }
        }

        item { SectionHeader("Ambient Reminders") }
        item {
            SettingsCard {
                ThemeGallery(
                    selectedId = settings.ambientThemeId.ifEmpty { settings.themeChoice },
                    onSelect = { choice ->
                        viewModel.updateSettings { s -> s.copy(ambientThemeId = choice) }
                    }
                )
            }
        }

        item { SectionHeader("Water Reminders") }
        item {
            SettingsCard {
                ThemeGallery(
                    selectedId = settings.waterThemeId.ifEmpty { settings.themeChoice },
                    onSelect = { choice ->
                        viewModel.updateSettings { s -> s.copy(waterThemeId = choice) }
                    }
                )
            }
        }
    }
}

@Composable
fun ThemeGallery(
    selectedId: String,
    onSelect: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    val items = buildList {
        add(ThemeItem("standard", "Standard", ColorTheme.defaultTheme))
        add(ThemeItem("random", "Random", null))
        BuiltInTheme.all.forEach { add(ThemeItem(it.id, it.name, it.theme)) }
    }

    LazyVerticalGrid(
        columns = GridCells.Adaptive(minSize = 76.dp),
        modifier = modifier.heightIn(max = 300.dp),
        horizontalArrangement = Arrangement.spacedBy(10.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        items(items) { item ->
            val isSelected = selectedId == item.id
            Column(
                modifier = Modifier.clickable { onSelect(item.id) },
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(5.dp)
            ) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(44.dp)
                        .clip(RoundedCornerShape(8.dp))
                        .then(
                            if (item.theme != null) {
                                Modifier.background(
                                    Brush.linearGradient(
                                        colors = listOf(
                                            item.theme.backgroundColor.copy(alpha = item.theme.backgroundOpacity),
                                            item.theme.backgroundColor.copy(alpha = item.theme.backgroundOpacity * 0.85f)
                                        )
                                    )
                                )
                            } else {
                                Modifier.background(
                                    Brush.sweepGradient(
                                        colors = listOf(
                                            Color(0xFF0984E3), Color(0xFF6C5CE7),
                                            Color(0xFFFD79A8), Color(0xFFE17055),
                                            Color(0xFF00B894), Color(0xFF0984E3)
                                        )
                                    )
                                )
                            }
                        )
                        .border(
                            width = if (isSelected) 2.dp else 1.dp,
                            color = if (isSelected) MaterialTheme.colorScheme.primary
                                    else MaterialTheme.colorScheme.outlineVariant,
                            shape = RoundedCornerShape(8.dp)
                        ),
                    contentAlignment = Alignment.Center
                ) {
                    if (item.theme == null) {
                        Icon(
                            Icons.Default.Shuffle,
                            contentDescription = null,
                            tint = Color.White,
                            modifier = Modifier.size(16.dp)
                        )
                    } else {
                        Box(
                            modifier = Modifier
                                .align(Alignment.BottomEnd)
                                .padding(4.dp)
                                .size(10.dp)
                                .clip(CircleShape)
                                .background(item.theme.accentColor)
                        )
                    }
                }
                Text(
                    text = item.name,
                    style = MaterialTheme.typography.labelSmall,
                    color = if (isSelected) MaterialTheme.colorScheme.primary
                            else MaterialTheme.colorScheme.onSurfaceVariant,
                    fontWeight = if (isSelected) FontWeight.SemiBold else FontWeight.Normal,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }
        }
    }
}

@Composable
fun ThemePreviewCard(theme: ColorTheme) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(120.dp)
            .clip(RoundedCornerShape(12.dp))
            .background(theme.backgroundGradient()),
        contentAlignment = Alignment.Center
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(
                "Time for a Break",
                style = MaterialTheme.typography.titleLarge,
                color = theme.textColor.copy(alpha = theme.textOpacity),
                fontWeight = FontWeight.Bold
            )
            Spacer(Modifier.height(4.dp))
            Text(
                "Look at something 20 feet away",
                style = MaterialTheme.typography.bodyMedium,
                color = theme.secondaryTextColor.copy(alpha = theme.secondaryTextOpacity)
            )
        }
    }
}

private data class ThemeItem(val id: String, val name: String, val theme: ColorTheme?)
