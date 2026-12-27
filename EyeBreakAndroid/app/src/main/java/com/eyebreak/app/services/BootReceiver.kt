package com.eyebreak.app.services

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.eyebreak.app.models.SettingsRepository
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.first

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            val pendingResult = goAsync()
            CoroutineScope(Dispatchers.IO).launch {
                try {
                    val repo = SettingsRepository(context)
                    val settings = repo.settingsFlow.first()
                    if (settings.autoStartTimer) {
                        TimerService.start(context)
                    }
                } finally {
                    pendingResult.finish()
                }
            }
        }
    }
}
