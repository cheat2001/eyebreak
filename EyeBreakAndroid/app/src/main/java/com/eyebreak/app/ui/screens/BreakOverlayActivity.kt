package com.eyebreak.app.ui.screens

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Bundle
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.runtime.mutableIntStateOf
import kotlinx.coroutines.delay
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.VisibilityOff
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.eyebreak.app.models.*
import com.eyebreak.app.services.TimerService
import com.eyebreak.app.ui.theme.EyeBreakTheme
import kotlin.math.cos
import kotlin.math.sin

class BreakOverlayActivity : ComponentActivity() {

    private val finishReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            finish()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        window.addFlags(
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        )

        val duration = intent.getIntExtra("duration", 20)
        val styleName = intent.getStringExtra("style") ?: "BLUR_SCREEN"
        val style = try { BreakStyle.valueOf(styleName) } catch (_: Exception) { BreakStyle.BLUR_SCREEN }
        val isPreview = intent.getBooleanExtra("preview", false)

        registerReceiver(
            finishReceiver,
            IntentFilter("com.eyebreak.BREAK_FINISHED"),
            RECEIVER_NOT_EXPORTED
        )

        setContent {
            EyeBreakTheme(dynamicColor = false) {
                val theme = ColorTheme.defaultTheme

                if (isPreview) {
                    var previewRemaining by remember { mutableIntStateOf(duration) }
                    LaunchedEffect(Unit) {
                        while (previewRemaining > 0) {
                            delay(1000)
                            previewRemaining--
                        }
                        finish()
                    }
                    BreakOverlayScreen(
                        duration = duration,
                        remaining = previewRemaining,
                        style = style,
                        theme = theme,
                        allowSkipping = true,
                        onSkip = { finish() }
                    )
                } else {
                    val timerState by TimerService.timerState.collectAsState()
                    BreakOverlayScreen(
                        duration = duration,
                        remaining = timerState.remainingSeconds,
                        style = style,
                        theme = theme,
                        allowSkipping = true,
                        onSkip = {
                            TimerService.skipBreak(this@BreakOverlayActivity)
                            finish()
                        }
                    )
                }
            }
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        try { unregisterReceiver(finishReceiver) } catch (_: Exception) {}
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        // Skip break on back press
        TimerService.skipBreak(this)
        finish()
    }
}

@Composable
fun BreakOverlayScreen(
    duration: Int,
    remaining: Int,
    style: BreakStyle,
    theme: ColorTheme,
    allowSkipping: Boolean,
    onSkip: () -> Unit
) {
    val tips = listOf(
        "Blink slowly a few times to refresh your eyes",
        "Let your shoulders drop and unclench your jaw",
        "Look out of a window and let your focus drift",
        "Roll your neck gently from side to side",
        "Take a slow, deep breath in — and out",
        "Stand up and stretch if you can"
    )
    val tip = remember { tips.random() }

    val enterAnim = remember { Animatable(0f) }
    LaunchedEffect(Unit) {
        enterAnim.animateTo(1f, animationSpec = tween(450))
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(theme.backgroundGradient())
            .alpha(enterAnim.value)
            .then(
                if (allowSkipping) Modifier.clickable(
                    interactionSource = remember { MutableInteractionSource() },
                    indication = null,
                    onClick = onSkip
                ) else Modifier
            ),
        contentAlignment = Alignment.Center
    ) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(32.dp),
            modifier = Modifier.padding(32.dp)
        ) {
            Spacer(Modifier.weight(1f))

            when (style) {
                BreakStyle.BLUR_SCREEN, BreakStyle.FLOATING_WINDOW -> {
                    StandardBreakContent(
                        remaining = remaining,
                        duration = duration,
                        tip = tip,
                        theme = theme
                    )
                }
                BreakStyle.EYE_EXERCISE -> {
                    EyeExerciseContent(
                        remaining = remaining,
                        duration = duration,
                        theme = theme
                    )
                }
            }

            Spacer(Modifier.weight(1f))

            // Controls
            if (allowSkipping) {
                Text(
                    text = "Press back or tap anywhere to skip",
                    style = MaterialTheme.typography.bodySmall,
                    color = theme.secondaryTextColor.copy(alpha = theme.secondaryTextOpacity * 0.7f)
                )
            }
        }
    }
}

@Composable
private fun StandardBreakContent(
    remaining: Int,
    duration: Int,
    tip: String,
    theme: ColorTheme
) {
    // Eye icon
    Box(contentAlignment = Alignment.Center) {
        Box(
            modifier = Modifier
                .size(140.dp)
                .clip(CircleShape)
                .background(Color.Transparent)
        ) {
            Canvas(modifier = Modifier.fillMaxSize()) {
                drawCircle(
                    color = theme.accentColor.copy(alpha = 0.3f),
                    radius = size.minDimension / 2,
                    style = Stroke(width = 2.dp.toPx())
                )
            }
        }
        Icon(
            Icons.Default.VisibilityOff,
            contentDescription = null,
            tint = theme.accentColor,
            modifier = Modifier.size(80.dp)
        )
    }

    // Title
    Text(
        "Time for a Break",
        style = MaterialTheme.typography.displaySmall,
        fontWeight = FontWeight.Bold,
        color = theme.textColor.copy(alpha = theme.textOpacity),
        textAlign = TextAlign.Center
    )

    // Subtitle and tip
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Text(
            "Look at something 20 feet away",
            style = MaterialTheme.typography.titleMedium,
            color = theme.textColor.copy(alpha = theme.textOpacity * 0.9f),
            textAlign = TextAlign.Center
        )
        Spacer(Modifier.height(8.dp))
        Text(
            tip,
            style = MaterialTheme.typography.bodyMedium,
            color = theme.secondaryTextColor.copy(alpha = theme.secondaryTextOpacity),
            textAlign = TextAlign.Center
        )
    }

    // Circular countdown
    CircularCountdown(
        remaining = remaining,
        duration = duration,
        theme = theme
    )
}

@Composable
private fun CircularCountdown(
    remaining: Int,
    duration: Int,
    theme: ColorTheme
) {
    val progress = if (duration > 0) remaining.toFloat() / duration else 0f
    val animatedProgress by animateFloatAsState(
        targetValue = progress,
        animationSpec = tween(1000, easing = LinearEasing),
        label = "progress"
    )

    Box(
        modifier = Modifier.size(140.dp),
        contentAlignment = Alignment.Center
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val strokeWidth = 8.dp.toPx()
            val diameter = size.minDimension - strokeWidth
            val topLeft = Offset(strokeWidth / 2, strokeWidth / 2)

            drawArc(
                color = theme.textColor.copy(alpha = 0.18f),
                startAngle = -90f,
                sweepAngle = 360f,
                useCenter = false,
                topLeft = topLeft,
                size = Size(diameter, diameter),
                style = Stroke(width = strokeWidth)
            )

            drawArc(
                color = theme.accentColor,
                startAngle = -90f,
                sweepAngle = animatedProgress * 360f,
                useCenter = false,
                topLeft = topLeft,
                size = Size(diameter, diameter),
                style = Stroke(width = strokeWidth, cap = StrokeCap.Round)
            )
        }

        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            val text = if (remaining >= 60)
                "%d:%02d".format(remaining / 60, remaining % 60)
            else
                "$remaining"

            Text(
                text,
                fontSize = if (remaining >= 60) 36.sp else 44.sp,
                fontWeight = FontWeight.Bold,
                color = theme.textColor.copy(alpha = theme.textOpacity)
            )
            Text(
                if (remaining >= 60) "remaining" else "seconds",
                style = MaterialTheme.typography.labelSmall,
                color = theme.secondaryTextColor.copy(alpha = theme.secondaryTextOpacity),
                letterSpacing = 2.sp
            )
        }
    }
}

@Composable
private fun EyeExerciseContent(
    remaining: Int,
    duration: Int,
    theme: ColorTheme
) {
    val directions = listOf(
        "Look at Center" to Offset(0f, 0f),
        "Look Left" to Offset(-1f, 0f),
        "Look at Center" to Offset(0f, 0f),
        "Look Right" to Offset(1f, 0f),
        "Look at Center" to Offset(0f, 0f),
        "Look Up" to Offset(0f, -1f),
        "Look at Center" to Offset(0f, 0f),
        "Look Down" to Offset(0f, 1f),
        "Look at Center" to Offset(0f, 0f),
        "Look Top-Left" to Offset(-0.7f, -0.7f),
        "Look at Center" to Offset(0f, 0f),
        "Look Top-Right" to Offset(0.7f, -0.7f),
        "Look at Center" to Offset(0f, 0f),
        "Look Bottom-Left" to Offset(-0.7f, 0.7f),
        "Look at Center" to Offset(0f, 0f),
        "Look Bottom-Right" to Offset(0.7f, 0.7f)
    )

    val phaseIndex by remember {
        derivedStateOf {
            val elapsed = duration - remaining
            (elapsed / 3) % directions.size
        }
    }
    val (directionName, directionOffset) = directions[phaseIndex]

    val animatedX by animateFloatAsState(
        targetValue = directionOffset.x,
        animationSpec = spring(dampingRatio = 0.7f, stiffness = 200f),
        label = "dotX"
    )
    val animatedY by animateFloatAsState(
        targetValue = directionOffset.y,
        animationSpec = spring(dampingRatio = 0.7f, stiffness = 200f),
        label = "dotY"
    )

    // Title
    Text(
        "Eye Exercise",
        style = MaterialTheme.typography.displaySmall,
        fontWeight = FontWeight.Bold,
        color = theme.textColor.copy(alpha = theme.textOpacity),
        textAlign = TextAlign.Center
    )

    // Exercise area
    Box(
        modifier = Modifier.size(300.dp),
        contentAlignment = Alignment.Center
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val radius = size.minDimension / 2 - 20.dp.toPx()
            val center = Offset(size.width / 2, size.height / 2)

            // Guide circle
            drawCircle(
                color = theme.textColor.copy(alpha = 0.2f),
                radius = radius,
                center = center,
                style = Stroke(width = 2.dp.toPx())
            )

            // Crosshairs
            drawLine(
                color = theme.textColor.copy(alpha = 0.1f),
                start = Offset(center.x - radius, center.y),
                end = Offset(center.x + radius, center.y),
                strokeWidth = 2.dp.toPx()
            )
            drawLine(
                color = theme.textColor.copy(alpha = 0.1f),
                start = Offset(center.x, center.y - radius),
                end = Offset(center.x, center.y + radius),
                strokeWidth = 2.dp.toPx()
            )

            // Center dot
            drawCircle(
                color = theme.textColor.copy(alpha = 0.3f),
                radius = 10.dp.toPx(),
                center = center
            )

            // Moving dot
            val dotCenter = Offset(
                center.x + animatedX * radius * 0.65f,
                center.y + animatedY * radius * 0.65f
            )
            drawCircle(
                color = Color.White,
                radius = 25.dp.toPx(),
                center = dotCenter
            )
        }
    }

    // Direction text
    Surface(
        shape = RoundedCornerShape(16.dp),
        color = theme.backgroundColor.copy(alpha = 0.2f)
    ) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            modifier = Modifier.padding(horizontal = 24.dp, vertical = 16.dp)
        ) {
            Text(
                directionName,
                style = MaterialTheme.typography.headlineSmall,
                fontWeight = FontWeight.Bold,
                color = Color.White,
                textAlign = TextAlign.Center
            )
            Spacer(Modifier.height(4.dp))
            Text(
                "Follow the moving dot with your eyes",
                style = MaterialTheme.typography.bodyMedium,
                color = theme.textColor.copy(alpha = theme.textOpacity * 0.9f),
                textAlign = TextAlign.Center
            )
        }
    }

    // Timer
    Surface(
        shape = RoundedCornerShape(12.dp),
        color = theme.backgroundColor.copy(alpha = 0.25f)
    ) {
        Text(
            "Break ends in: ${remaining}s",
            style = MaterialTheme.typography.titleMedium,
            fontWeight = FontWeight.SemiBold,
            color = theme.textColor.copy(alpha = theme.textOpacity),
            modifier = Modifier.padding(horizontal = 24.dp, vertical = 12.dp)
        )
    }
}
