package com.thesauros.thesauros

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

class ThesaurosWidgetProvider : AppWidgetProvider() {
    companion object {
        const val ACTION_THESY_HELLO = "com.thesauros.thesauros.ACTION_THESY_HELLO"

        private val HELLO_LINES_ID = listOf(
            "Halo! ✨",
            "Hai! Petimu aman ✨",
            "Halo! Yuk catat jajan",
            "Hai! Thesy jaga peti",
        )

        private val HELLO_LINES_EN = listOf(
            "Hello! ✨",
            "Hi! Your chest is safe ✨",
            "Hey! Log your spend",
            "Hi! Thesy's on guard",
        )

        private val helloIndex = AtomicInteger(0)
        private val resetScheduler = Executors.newSingleThreadScheduledExecutor()
        private val helloLock = Any()

        private var pendingReset: ScheduledFuture<*>? = null
        private var pendingBroadcast: PendingResult? = null
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_THESY_HELLO) {
            val appContext = context.applicationContext
            val pendingResult = goAsync()

            MonthlyRecapScheduler.ioExecutor.execute {
                val lines = if (ThesaurosWidgetStore.isEnglish(appContext)) {
                    HELLO_LINES_EN
                } else {
                    HELLO_LINES_ID
                }
                val greeting = lines[helloIndex.getAndIncrement() % lines.size]
                ThesaurosWidgetStore.updateAllWidgets(appContext, helloGreeting = greeting)
                synchronized(helloLock) {
                    pendingReset?.cancel(false)
                    pendingBroadcast?.finish()
                    pendingBroadcast = pendingResult
                    pendingReset = resetScheduler.schedule(
                        {
                            try {
                                ThesaurosWidgetStore.updateAllWidgets(
                                    appContext,
                                    helloGreeting = null,
                                )
                            } finally {
                                synchronized(helloLock) {
                                    if (pendingBroadcast === pendingResult) {
                                        pendingBroadcast = null
                                        pendingReset = null
                                    }
                                }
                                pendingResult.finish()
                            }
                        },
                        2600L,
                        TimeUnit.MILLISECONDS,
                    )
                }
            }
            return
        }
        super.onReceive(context, intent)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val appContext = context.applicationContext
        val pendingResult = goAsync()
        MonthlyRecapScheduler.ioExecutor.execute {
            try {
                ThesaurosWidgetStore.updateAllWidgets(appContext)
            } finally {
                pendingResult.finish()
            }
        }
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        val appContext = context.applicationContext
        MonthlyRecapScheduler.ioExecutor.execute {
            ThesaurosWidgetStore.updateAllWidgets(appContext)
        }
    }
}
