package com.thesauros.thesauros

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class MonthlyRecapReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        val appContext = context.applicationContext
        val pendingResult = goAsync()

        MonthlyRecapScheduler.ioExecutor.execute {
            try {
                when (action) {
                    Intent.ACTION_BOOT_COMPLETED,
                    Intent.ACTION_MY_PACKAGE_REPLACED,
                    -> {
                        MonthlyRecapScheduler.scheduleNext(appContext)
                        ThesaurosWidgetStore.updateAllWidgets(appContext)
                    }
                    MonthlyRecapScheduler.ACTION_MONTHLY_RECAP -> {
                        MonthlyRecapScheduler.handleScheduledRecap(appContext)
                    }
                }
            } finally {
                pendingResult.finish()
            }
        }
    }
}
