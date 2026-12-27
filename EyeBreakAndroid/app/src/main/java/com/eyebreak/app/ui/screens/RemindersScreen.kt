package com.eyebreak.app.ui.screens

import androidx.compose.animation.core.*
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.RemoveRedEye
import androidx.compose.material.icons.filled.WaterDrop
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import com.eyebreak.app.models.*
import com.eyebreak.app.services.TimerViewModel
import com.eyebreak.app.ui.components.*
import kotlinx.coroutines.delay

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun RemindersScreen(viewModel: TimerViewModel) {
    val settings by viewModel.settings.collectAsState()
    var showAmbientPreview by remember { mutableStateOf(false) }
    var showWaterPreview by remember { mutableStateOf(false) }

    if (showAmbientPreview) {
        AmbientReminderPreviewDialog(
            style = settings.ambientReminderStyle,
            customMessage = if (settings.useCustomReminder) settings.customReminderMessage else null,
            durationSeconds = settings.ambientReminderDurationSeconds,
            onDismiss = { showAmbientPreview = false }
        )
    }

    if (showWaterPreview) {
        WaterReminderPreviewDialog(
            style = settings.waterReminderStyle,
            customMessage = if (settings.useCustomWaterReminder) settings.customWaterReminderMessage else null,
            onDismiss = { showWaterPreview = false }
        )
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(bottom = 24.dp)
    ) {
        // Ambient Reminders
        item { SectionHeader("Ambient") }
        item {
            SettingsCard {
                SettingsToggleRow(
                    title = "Ambient Reminders",
                    subtitle = "A small nudge to blink or look away, without stopping your work",
                    checked = settings.ambientRemindersEnabled,
                    onCheckedChange = {
                        viewModel.updateSettings { s -> s.copy(ambientRemindersEnabled = it) }
                    }
                )

                if (settings.ambientRemindersEnabled) {
                    Divider(modifier = Modifier.padding(vertical = 8.dp))

                    Text(
                        "Style",
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(Modifier.height(8.dp))

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        AmbientReminderStyle.entries.forEach { style ->
                            FilterChip(
                                selected = settings.ambientReminderStyle == style,
                                onClick = {
                                    viewModel.updateSettings { s -> s.copy(ambientReminderStyle = style) }
                                },
                                label = { Text(style.displayName) },
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }

                    Spacer(Modifier.height(8.dp))

                    SliderCard(
                        title = "Remind Every",
                        value = settings.ambientReminderIntervalMinutes,
                        unit = "min",
                        valueRange = 1f..15f,
                        onValueChange = {
                            viewModel.updateSettings { s -> s.copy(ambientReminderIntervalMinutes = it) }
                        }
                    )

                    SliderCard(
                        title = "Stay on Screen",
                        value = settings.ambientReminderDurationSeconds,
                        unit = "sec",
                        valueRange = 3f..15f,
                        onValueChange = {
                            viewModel.updateSettings { s -> s.copy(ambientReminderDurationSeconds = it) }
                        }
                    )

                    Divider(modifier = Modifier.padding(vertical = 8.dp))

                    SettingsToggleRow(
                        title = "Use My Own Reminder",
                        checked = settings.useCustomReminder,
                        onCheckedChange = {
                            viewModel.updateSettings { s -> s.copy(useCustomReminder = it) }
                        }
                    )

                    if (settings.useCustomReminder) {
                        Spacer(Modifier.height(8.dp))
                        OutlinedTextField(
                            value = settings.customReminderMessage,
                            onValueChange = { msg ->
                                viewModel.updateSettings { s -> s.copy(customReminderMessage = msg) }
                            },
                            label = { Text("Message") },
                            placeholder = { Text("Take a deep breath") },
                            modifier = Modifier.fillMaxWidth(),
                            singleLine = true
                        )
                    }

                    Spacer(Modifier.height(12.dp))
                    OutlinedButton(
                        onClick = { showAmbientPreview = true },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Icon(Icons.Default.PlayArrow, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(8.dp))
                        Text("Show a Reminder Now")
                    }
                }
            }
        }

        // Water Reminders
        item { SectionHeader("Water") }
        item {
            SettingsCard {
                SettingsToggleRow(
                    title = "Water Reminders",
                    subtitle = "Stay hydrated through long sessions",
                    checked = settings.waterReminderEnabled,
                    onCheckedChange = {
                        viewModel.updateSettings { s -> s.copy(waterReminderEnabled = it) }
                    }
                )

                if (settings.waterReminderEnabled) {
                    Divider(modifier = Modifier.padding(vertical = 8.dp))

                    Text(
                        "Remind Every",
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(Modifier.height(8.dp))

                    val intervals = listOf(30 to "30 minutes", 45 to "45 minutes", 60 to "1 hour", 90 to "1.5 hours", 120 to "2 hours")
                    var expanded by remember { mutableStateOf(false) }
                    val selectedLabel = intervals.find { it.first == settings.waterReminderIntervalMinutes }?.second
                        ?: "${settings.waterReminderIntervalMinutes} min"

                    ExposedDropdownMenuBox(
                        expanded = expanded,
                        onExpandedChange = { expanded = !expanded }
                    ) {
                        OutlinedTextField(
                            value = selectedLabel,
                            onValueChange = {},
                            readOnly = true,
                            trailingIcon = { ExposedDropdownMenuDefaults.TrailingIcon(expanded = expanded) },
                            modifier = Modifier
                                .fillMaxWidth()
                                .menuAnchor()
                        )
                        ExposedDropdownMenu(
                            expanded = expanded,
                            onDismissRequest = { expanded = false }
                        ) {
                            intervals.forEach { (minutes, label) ->
                                DropdownMenuItem(
                                    text = { Text(label) },
                                    onClick = {
                                        viewModel.updateSettings { s -> s.copy(waterReminderIntervalMinutes = minutes) }
                                        expanded = false
                                    }
                                )
                            }
                        }
                    }

                    Spacer(Modifier.height(12.dp))

                    Text(
                        "Show As",
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(Modifier.height(8.dp))

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        WaterReminderStyle.entries.forEach { style ->
                            FilterChip(
                                selected = settings.waterReminderStyle == style,
                                onClick = {
                                    viewModel.updateSettings { s -> s.copy(waterReminderStyle = style) }
                                },
                                label = { Text(style.displayName) },
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }

                    Divider(modifier = Modifier.padding(vertical = 8.dp))

                    SettingsToggleRow(
                        title = "Use My Own Reminder",
                        checked = settings.useCustomWaterReminder,
                        onCheckedChange = {
                            viewModel.updateSettings { s -> s.copy(useCustomWaterReminder = it) }
                        }
                    )

                    if (settings.useCustomWaterReminder) {
                        Spacer(Modifier.height(8.dp))
                        OutlinedTextField(
                            value = settings.customWaterReminderMessage,
                            onValueChange = { msg ->
                                viewModel.updateSettings { s -> s.copy(customWaterReminderMessage = msg) }
                            },
                            label = { Text("Message") },
                            placeholder = { Text("Time to hydrate") },
                            modifier = Modifier.fillMaxWidth(),
                            singleLine = true
                        )
                    }

                    Spacer(Modifier.height(12.dp))
                    OutlinedButton(
                        onClick = { showWaterPreview = true },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Icon(Icons.Default.PlayArrow, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(8.dp))
                        Text("Show a Water Reminder Now")
                    }

                    Spacer(Modifier.height(4.dp))
                    Text(
                        settings.waterReminderStyle.description,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }
    }
}

@Composable
private fun AmbientReminderPreviewDialog(
    style: AmbientReminderStyle,
    customMessage: String?,
    durationSeconds: Int,
    onDismiss: () -> Unit
) {
    val accentColor = Color(0xFF6C5CE7)
    val bgColor = Color(0xFF2D1B69)
    var remaining by remember { mutableIntStateOf(durationSeconds) }
    val ringProgress by animateFloatAsState(
        targetValue = remaining.toFloat() / durationSeconds,
        animationSpec = tween(1000, easing = LinearEasing),
        label = "ring"
    )

    LaunchedEffect(Unit) {
        while (remaining > 0) {
            delay(1000)
            remaining--
        }
        onDismiss()
    }

    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(usePlatformDefaultWidth = false)
    ) {
        when (style) {
            AmbientReminderStyle.FACE -> {
                Column(
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(10.dp),
                    modifier = Modifier.padding(24.dp)
                ) {
                    FaceBadge(
                        accentColor = accentColor,
                        bgColor = bgColor,
                        ringProgress = ringProgress
                    )
                    CaptionPill(
                        text = customMessage?.ifBlank { null } ?: "Time to blink & look away",
                        bgColor = bgColor
                    )
                }
            }
            AmbientReminderStyle.BANNER -> {
                BannerCard(
                    message = customMessage?.ifBlank { null } ?: "Time to blink & look away",
                    subtitle = "Rest your eyes for a moment",
                    accentColor = accentColor,
                    bgColor = bgColor,
                    ringProgress = ringProgress,
                    remaining = remaining,
                    onDismiss = onDismiss
                )
            }
        }
    }
}

@Composable
private fun FaceBadge(
    accentColor: Color,
    bgColor: Color,
    ringProgress: Float
) {
    val infiniteTransition = rememberInfiniteTransition(label = "face")

    val blinkScale by infiniteTransition.animateFloat(
        initialValue = 1f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = keyframes {
                durationMillis = 3000
                1f at 0
                1f at 2500
                0.08f at 2620
                0.08f at 2750
                1f at 2870
                1f at 3000
            },
            repeatMode = RepeatMode.Restart
        ),
        label = "blink"
    )

    val badgeSize = 90.dp
    val faceSize = 70.dp

    Box(
        modifier = Modifier.size(badgeSize),
        contentAlignment = Alignment.Center
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val cx = size.width / 2
            val cy = size.height / 2
            val outerRadius = size.minDimension / 2

            // Dark outer ring
            drawCircle(
                color = bgColor,
                radius = outerRadius,
                center = Offset(cx, cy)
            )
            drawCircle(
                color = Color.Black.copy(alpha = 0.38f),
                radius = outerRadius,
                center = Offset(cx, cy)
            )

            // Countdown ring
            val ringStroke = 2.5.dp.toPx()
            val ringRadius = outerRadius - ringStroke
            val ringRect = androidx.compose.ui.geometry.Size(ringRadius * 2, ringRadius * 2)
            val ringTopLeft = Offset(cx - ringRadius, cy - ringRadius)
            drawArc(
                color = Color.White.copy(alpha = 0.55f),
                startAngle = -90f,
                sweepAngle = ringProgress * 360f,
                useCenter = false,
                topLeft = ringTopLeft,
                size = ringRect,
                style = androidx.compose.ui.graphics.drawscope.Stroke(
                    width = ringStroke,
                    cap = androidx.compose.ui.graphics.StrokeCap.Round
                )
            )

            // Inner face circle with gradient
            val faceR = faceSize.toPx() / 2
            drawCircle(
                color = accentColor,
                radius = faceR,
                center = Offset(cx, cy)
            )
            drawCircle(
                color = bgColor.copy(alpha = 0.35f),
                radius = faceR,
                center = Offset(cx, cy)
            )
            // Glass border
            drawCircle(
                color = Color.White.copy(alpha = 0.22f),
                radius = faceR,
                center = Offset(cx, cy),
                style = androidx.compose.ui.graphics.drawscope.Stroke(width = 1.dp.toPx())
            )

            // Eyes
            val eyeY = cy - faceR * 0.08f
            val eyeSpacing = faceR * 0.32f
            val eyeW = 4.dp.toPx()
            val eyeH = 6.5.dp.toPx() * blinkScale
            val ink = Color.White.copy(alpha = 0.92f)

            // Left eye
            drawOval(
                color = ink,
                topLeft = Offset(cx - eyeSpacing - eyeW, eyeY - eyeH / 2),
                size = androidx.compose.ui.geometry.Size(eyeW * 2, eyeH)
            )
            // Right eye
            drawOval(
                color = ink,
                topLeft = Offset(cx + eyeSpacing - eyeW, eyeY - eyeH / 2),
                size = androidx.compose.ui.geometry.Size(eyeW * 2, eyeH)
            )

            // Smile
            val smileY = cy + faceR * 0.3f
            val smileW = faceR * 0.32f
            val smileH = faceR * 0.16f
            drawArc(
                color = ink,
                startAngle = 10f,
                sweepAngle = 160f,
                useCenter = false,
                topLeft = Offset(cx - smileW, smileY - smileH),
                size = androidx.compose.ui.geometry.Size(smileW * 2, smileH * 2),
                style = androidx.compose.ui.graphics.drawscope.Stroke(
                    width = 2.dp.toPx(),
                    cap = androidx.compose.ui.graphics.StrokeCap.Round
                )
            )
        }
    }
}

@Composable
private fun CaptionPill(text: String, bgColor: Color) {
    Text(
        text,
        style = MaterialTheme.typography.labelMedium,
        fontWeight = FontWeight.SemiBold,
        color = Color.White,
        textAlign = TextAlign.Center,
        modifier = Modifier
            .clip(RoundedCornerShape(13.dp))
            .background(
                Color.Black.copy(alpha = 0.7f)
            )
            .padding(horizontal = 14.dp, vertical = 7.dp)
    )
}

@Composable
private fun BannerCard(
    message: String,
    subtitle: String,
    accentColor: Color,
    bgColor: Color,
    ringProgress: Float,
    remaining: Int,
    onDismiss: () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth(0.92f)
            .wrapContentHeight(),
        shape = RoundedCornerShape(28.dp),
        colors = CardDefaults.cardColors(containerColor = bgColor),
        elevation = CardDefaults.cardElevation(defaultElevation = 12.dp)
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 22.dp, vertical = 18.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            // Icon with progress ring
            Box(
                modifier = Modifier.size(72.dp),
                contentAlignment = Alignment.Center
            ) {
                Canvas(modifier = Modifier.fillMaxSize()) {
                    val cx = size.width / 2
                    val cy = size.height / 2
                    val r = size.minDimension / 2

                    drawCircle(color = accentColor.copy(alpha = 0.2f), radius = r - 4.dp.toPx())

                    val ringStroke = 2.5.dp.toPx()
                    val ringR = r - 1.dp.toPx()
                    drawArc(
                        color = accentColor.copy(alpha = 0.8f),
                        startAngle = -90f,
                        sweepAngle = ringProgress * 360f,
                        useCenter = false,
                        topLeft = Offset(cx - ringR, cy - ringR),
                        size = androidx.compose.ui.geometry.Size(ringR * 2, ringR * 2),
                        style = androidx.compose.ui.graphics.drawscope.Stroke(
                            width = ringStroke,
                            cap = androidx.compose.ui.graphics.StrokeCap.Round
                        )
                    )
                }
                Icon(
                    Icons.Default.RemoveRedEye,
                    contentDescription = null,
                    tint = Color.White.copy(alpha = 0.9f),
                    modifier = Modifier.size(32.dp)
                )
            }

            // Message
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    message,
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.SemiBold,
                    color = Color.White.copy(alpha = 0.95f),
                    lineHeight = 20.sp
                )
                Spacer(Modifier.height(3.dp))
                Text(
                    subtitle,
                    style = MaterialTheme.typography.bodySmall,
                    color = Color.White.copy(alpha = 0.6f)
                )
            }

            // Countdown + close
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Box(
                    modifier = Modifier
                        .size(34.dp)
                        .clip(CircleShape)
                        .background(Color.White.copy(alpha = 0.1f)),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        "$remaining",
                        style = MaterialTheme.typography.labelLarge,
                        fontWeight = FontWeight.Medium,
                        color = Color.White.copy(alpha = 0.9f)
                    )
                }
                IconButton(
                    onClick = onDismiss,
                    modifier = Modifier.size(30.dp)
                ) {
                    Icon(
                        Icons.Default.Close,
                        contentDescription = "Dismiss",
                        tint = Color.White.copy(alpha = 0.7f),
                        modifier = Modifier.size(14.dp)
                    )
                }
            }
        }
    }
}

@Composable
private fun WaterReminderPreviewDialog(
    style: WaterReminderStyle,
    customMessage: String?,
    onDismiss: () -> Unit
) {
    val waterColor = Color(0xFF74B9FF)
    val bgColor = Color(0xFF0A2A5A)
    val duration = 8
    var remaining by remember { mutableIntStateOf(duration) }
    val fillProgress by animateFloatAsState(
        targetValue = 1f - remaining.toFloat() / duration,
        animationSpec = tween(1000, easing = LinearEasing),
        label = "fill"
    )

    LaunchedEffect(Unit) {
        while (remaining > 0) {
            delay(1000)
            remaining--
        }
        onDismiss()
    }

    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(usePlatformDefaultWidth = false)
    ) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(10.dp),
            modifier = Modifier.padding(24.dp)
        ) {
            WaterDropCharacter(
                waterColor = waterColor,
                bgColor = bgColor,
                fillLevel = 0.45f + fillProgress * 0.52f
            )
            CaptionPill(
                text = customMessage?.ifBlank { null } ?: "Time to hydrate!",
                bgColor = bgColor
            )
        }
    }
}

@Composable
private fun WaterDropCharacter(
    waterColor: Color,
    bgColor: Color,
    fillLevel: Float
) {
    val infiniteTransition = rememberInfiniteTransition(label = "water")
    val wavePhase by infiniteTransition.animateFloat(
        initialValue = 0f,
        targetValue = 6.2832f,
        animationSpec = infiniteRepeatable(
            animation = tween(2400, easing = LinearEasing),
            repeatMode = RepeatMode.Restart
        ),
        label = "wave"
    )
    val blinkScale by infiniteTransition.animateFloat(
        initialValue = 1f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = keyframes {
                durationMillis = 4000
                1f at 0
                1f at 3500
                0.08f at 3600
                0.08f at 3720
                1f at 3850
                1f at 4000
            },
            repeatMode = RepeatMode.Restart
        ),
        label = "blink"
    )

    val dropWidth = 82.dp
    val dropHeight = 110.dp

    Box(
        modifier = Modifier.size(dropWidth, dropHeight),
        contentAlignment = Alignment.Center
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val w = size.width
            val h = size.height
            val radius = w / 2
            val bellyCenter = Offset(w / 2, h - radius)
            val tip = Offset(w / 2, 0f)

            // Drop outline path
            val dropPath = androidx.compose.ui.graphics.Path().apply {
                moveTo(tip.x, tip.y)
                cubicTo(
                    tip.x + w * 0.08f, h * 0.24f,
                    w, bellyCenter.y - radius * 0.92f,
                    w, bellyCenter.y
                )
                // Bottom arc
                val arcRect = androidx.compose.ui.geometry.Rect(
                    0f, bellyCenter.y - radius, w, bellyCenter.y + radius
                )
                arcTo(arcRect, 0f, 180f, false)
                cubicTo(
                    0f, bellyCenter.y - radius * 0.92f,
                    tip.x - w * 0.08f, h * 0.24f,
                    tip.x, tip.y
                )
                close()
            }

            // Dark fill for empty part
            drawPath(dropPath, color = bgColor)
            drawPath(dropPath, color = Color.Black.copy(alpha = 0.38f))

            // Water fill (clipped to drop shape)
            val waterSurface = h - h * fillLevel.coerceIn(0f, 1f)
            val waterPath = androidx.compose.ui.graphics.Path().apply {
                moveTo(0f, h)
                lineTo(0f, waterSurface)
                var x = 0f
                while (x <= w) {
                    val rel = x / w
                    val waveY = waterSurface + kotlin.math.sin(rel * Math.PI * 2.5 + wavePhase).toFloat() * 3.dp.toPx()
                    lineTo(x, waveY)
                    x += 2f
                }
                lineTo(w, h)
                close()
            }

            clipPath(dropPath) {
                drawPath(waterPath, color = waterColor)
                // Second wave for depth
                val wave2 = androidx.compose.ui.graphics.Path().apply {
                    moveTo(0f, h)
                    lineTo(0f, waterSurface + 2.dp.toPx())
                    var x2 = 0f
                    while (x2 <= w) {
                        val rel = x2 / w
                        val waveY = waterSurface + 2.dp.toPx() +
                            kotlin.math.sin(rel * Math.PI * 2.0 + wavePhase * 0.7 + 1.6).toFloat() * 2.5.dp.toPx()
                        lineTo(x2, waveY)
                        x2 += 2f
                    }
                    lineTo(w, h)
                    close()
                }
                drawPath(wave2, color = Color.White.copy(alpha = 0.16f))
            }

            // Highlight on the drop
            drawOval(
                color = Color.White.copy(alpha = 0.3f),
                topLeft = Offset(w * 0.26f, h * 0.35f),
                size = androidx.compose.ui.geometry.Size(5.dp.toPx(), 10.dp.toPx())
            )

            // Drop border
            drawPath(
                dropPath,
                color = Color.White.copy(alpha = 0.22f),
                style = androidx.compose.ui.graphics.drawscope.Stroke(width = 1.dp.toPx())
            )

            // Face (in the belly area)
            val faceCx = w / 2
            val faceCy = bellyCenter.y + radius * 0.05f
            val ink = Color.White.copy(alpha = 0.92f)

            // Eyes
            val eyeW = 3.5.dp.toPx()
            val eyeH = 5.5.dp.toPx() * blinkScale
            val eyeSpacing = radius * 0.28f
            val eyeY = faceCy - radius * 0.12f

            drawOval(
                color = ink,
                topLeft = Offset(faceCx - eyeSpacing - eyeW, eyeY - eyeH / 2),
                size = androidx.compose.ui.geometry.Size(eyeW * 2, eyeH)
            )
            drawOval(
                color = ink,
                topLeft = Offset(faceCx + eyeSpacing - eyeW, eyeY - eyeH / 2),
                size = androidx.compose.ui.geometry.Size(eyeW * 2, eyeH)
            )

            // Smile
            val smileY = faceCy + radius * 0.18f
            val smileW = radius * 0.25f
            val smileH = radius * 0.12f
            drawArc(
                color = ink,
                startAngle = 10f,
                sweepAngle = 160f,
                useCenter = false,
                topLeft = Offset(faceCx - smileW, smileY - smileH),
                size = androidx.compose.ui.geometry.Size(smileW * 2, smileH * 2),
                style = androidx.compose.ui.graphics.drawscope.Stroke(
                    width = 2.dp.toPx(),
                    cap = androidx.compose.ui.graphics.StrokeCap.Round
                )
            )
        }
    }
}

