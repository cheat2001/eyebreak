package com.eyebreak.app.services

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import androidx.core.app.NotificationCompat
import com.eyebreak.app.MainActivity
import com.eyebreak.app.R

object NotificationHelper {
    const val TIMER_CHANNEL_ID = "eyebreak_timer"
    const val BREAK_CHANNEL_ID = "eyebreak_breaks"
    const val WATER_CHANNEL_ID = "eyebreak_water"
    const val AMBIENT_CHANNEL_ID = "eyebreak_ambient"

    const val TIMER_NOTIFICATION_ID = 1001
    const val BREAK_NOTIFICATION_ID = 1002
    const val WATER_NOTIFICATION_ID = 1003
    const val AMBIENT_NOTIFICATION_ID = 1004

    const val ACTION_TAKE_BREAK = "com.eyebreak.ACTION_TAKE_BREAK"
    const val ACTION_PAUSE = "com.eyebreak.ACTION_PAUSE"
    const val ACTION_STOP = "com.eyebreak.ACTION_STOP"
    const val ACTION_SKIP_BREAK = "com.eyebreak.ACTION_SKIP_BREAK"
    const val ACTION_RESUME = "com.eyebreak.ACTION_RESUME"

    fun createChannels(context: Context) {
        val manager = context.getSystemService(NotificationManager::class.java)

        val timerChannel = NotificationChannel(
            TIMER_CHANNEL_ID,
            context.getString(R.string.timer_channel_name),
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = context.getString(R.string.timer_channel_description)
            setShowBadge(false)
        }

        val breakChannel = NotificationChannel(
            BREAK_CHANNEL_ID,
            context.getString(R.string.break_channel_name),
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = context.getString(R.string.break_channel_description)
            enableVibration(true)
        }

        val waterChannel = NotificationChannel(
            WATER_CHANNEL_ID,
            context.getString(R.string.water_channel_name),
            NotificationManager.IMPORTANCE_DEFAULT
        ).apply {
            description = context.getString(R.string.water_channel_description)
        }

        val ambientChannel = NotificationChannel(
            AMBIENT_CHANNEL_ID,
            context.getString(R.string.ambient_channel_name),
            NotificationManager.IMPORTANCE_DEFAULT
        ).apply {
            description = context.getString(R.string.ambient_channel_description)
        }

        manager.createNotificationChannels(
            listOf(timerChannel, breakChannel, waterChannel, ambientChannel)
        )
    }

    fun buildTimerNotification(
        context: Context,
        title: String,
        text: String,
        isWorking: Boolean
    ): NotificationCompat.Builder {
        val openIntent = PendingIntent.getActivity(
            context, 0,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(context, TIMER_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_menu_view)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(openIntent)
            .setOngoing(true)
            .setSilent(true)
            .setOnlyAlertOnce(true)

        if (isWorking) {
            val breakIntent = PendingIntent.getBroadcast(
                context, 0,
                Intent(ACTION_TAKE_BREAK).setPackage(context.packageName),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val pauseIntent = PendingIntent.getBroadcast(
                context, 1,
                Intent(ACTION_PAUSE).setPackage(context.packageName),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val stopIntent = PendingIntent.getBroadcast(
                context, 2,
                Intent(ACTION_STOP).setPackage(context.packageName),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            builder.addAction(0, "Break Now", breakIntent)
            builder.addAction(0, "Pause", pauseIntent)
            builder.addAction(0, "Stop", stopIntent)
        }

        return builder
    }

    fun buildBreakNotification(context: Context, remaining: Int): NotificationCompat.Builder {
        val skipIntent = PendingIntent.getBroadcast(
            context, 3,
            Intent(ACTION_SKIP_BREAK).setPackage(context.packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(context, BREAK_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_menu_view)
            .setContentTitle("Time for a Break")
            .setContentText("Look at something 20 feet away - ${remaining}s remaining")
            .setOngoing(true)
            .setSilent(true)
            .setOnlyAlertOnce(true)
            .addAction(0, "Skip Break", skipIntent)
    }

    fun buildWaterNotification(context: Context): NotificationCompat.Builder {
        val openIntent = PendingIntent.getActivity(
            context, 4,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(context, WATER_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_menu_view)
            .setContentTitle("Water Reminder")
            .setContentText("Time to drink some water! Stay hydrated.")
            .setContentIntent(openIntent)
            .setAutoCancel(true)
    }

    fun buildAmbientNotification(context: Context, message: String): NotificationCompat.Builder {
        val openIntent = PendingIntent.getActivity(
            context, 5,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(context, AMBIENT_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_menu_view)
            .setContentTitle("Reminder")
            .setContentText(message)
            .setContentIntent(openIntent)
            .setAutoCancel(true)
    }
}
