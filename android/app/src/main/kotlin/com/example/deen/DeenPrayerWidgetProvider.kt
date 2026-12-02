package com.example.deen

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class DeenPrayerWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.deen_prayer_widget).apply {
                setTextViewText(R.id.widget_location, widgetData.getString("widget_location", "DEEN • Prayer Times"))
                setTextViewText(R.id.widget_fajr, widgetData.getString("widget_fajr", "—:—"))
                setTextViewText(R.id.widget_dhuhr, widgetData.getString("widget_dhuhr", "—:—"))
                setTextViewText(R.id.widget_asr, widgetData.getString("widget_asr", "—:—"))
                setTextViewText(R.id.widget_maghrib, widgetData.getString("widget_maghrib", "—:—"))
                setTextViewText(R.id.widget_isha, widgetData.getString("widget_isha", "—:—"))
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}