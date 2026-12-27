package com.daylist.daylist

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class DaylistWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.daylist_widget).apply {
                val dateLabel = widgetData.getString("today_date", "Daylist") ?: "Daylist"
                val todayCount = widgetData.getInt("today_count", 0)
                val overdueCount = widgetData.getInt("overdue_count", 0)
                val extraCount = widgetData.getInt("extra_count", 0)

                val subtitle = if (overdueCount > 0) {
                    "$dateLabel · $overdueCount overdue"
                } else {
                    dateLabel
                }

                setTextViewText(R.id.widget_date, subtitle)
                setTextViewText(R.id.widget_badge, "$todayCount")

                val taskIds = intArrayOf(
                    R.id.widget_task_1,
                    R.id.widget_task_2,
                    R.id.widget_task_3,
                    R.id.widget_task_4,
                    R.id.widget_task_5
                )

                var visibleCount = 0
                for (i in taskIds.indices) {
                    val text = widgetData.getString("task_${i + 1}", "") ?: ""
                    if (text.isNotBlank()) {
                        visibleCount++
                        setViewVisibility(taskIds[i], View.VISIBLE)
                        setTextViewText(taskIds[i], text)
                        val color = if (text.startsWith("! ")) {
                            Color.parseColor("#F87171")
                        } else {
                            Color.parseColor("#F3F5F8")
                        }
                        setTextColor(taskIds[i], color)
                    } else {
                        setViewVisibility(taskIds[i], View.GONE)
                    }
                }

                setViewVisibility(
                    R.id.widget_empty,
                    if (visibleCount == 0) View.VISIBLE else View.GONE
                )

                if (extraCount > 0) {
                    setViewVisibility(R.id.widget_extra, View.VISIBLE)
                    setTextViewText(R.id.widget_extra, "+$extraCount more")
                } else {
                    setViewVisibility(R.id.widget_extra, View.GONE)
                }

                val launchIntent = Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
                val pendingIntent = PendingIntent.getActivity(
                    context,
                    0,
                    launchIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
